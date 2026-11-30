import hashlib
import importlib.util
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

HERE = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(HERE))
ADAPTER = HERE / "flutter_phase_adapter.py"
spec = importlib.util.spec_from_file_location("lumo_external_phase_adapter", ADAPTER)
adapter = importlib.util.module_from_spec(spec)
spec.loader.exec_module(adapter)

class PhaseAdapterTests(unittest.TestCase):
    def fixture(self, root, exit_code):
        real = root / "real flutter"
        real.write_text("#!/usr/bin/env python3\nimport json,os,sys\nfrom pathlib import Path\nPath(os.environ['LUMO_TEST_ARGS']).write_text(json.dumps(sys.argv[1:]))\nraise SystemExit(" + str(exit_code) + ")\n")
        real.chmod(0o755)
        config = root / "config.json"
        config.write_text(json.dumps({"real_flutter": str(real), "real_flutter_sha256": adapter.sha(real)}))
        environment = os.environ.copy()
        environment.update(LUMO_PHASE_CONFIG=str(config), LUMO_TEST_ARGS=str(root / "args.json"),
                           PYTHONDONTWRITEBYTECODE="1")
        return environment

    def test_non_apk_non_pub_invocation_preserves_every_argument_and_exit_status(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            environment = self.fixture(root, 17)
            args = ["create", "--no-pub", "--platforms", "android", "path with spaces"]
            result = subprocess.run([sys.executable, "-B", str(ADAPTER), *args], env=environment,
                                    cwd=root, capture_output=True, text=True)
            self.assertEqual(result.returncode, 17)
            self.assertEqual(json.loads((root / "args.json").read_text()), args)
            self.assertFalse((root / "native-consumed.json").exists())

    def test_failed_real_pub_never_creates_a_consumed_phase(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            environment = self.fixture(root, 23)
            result = subprocess.run([sys.executable, "-B", str(ADAPTER), "pub", "get", "--enforce-lockfile"],
                                    env=environment, cwd=root, capture_output=True, text=True)
            self.assertEqual(result.returncode, 23)
            self.assertFalse((root / "native-consumed.json").exists())
            self.assertNotIn("waiting at", result.stdout)

    def test_successful_pub_without_source_proof_cannot_create_a_phase(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            environment = self.fixture(root, 0)
            result = subprocess.run([sys.executable, "-B", str(ADAPTER), "pub", "get", "--enforce-lockfile"],
                                    env=environment, cwd=root, capture_output=True, text=True)
            self.assertEqual(result.returncode, 1)
            self.assertIn("[LUMO PHASE] STOP:", result.stderr)
            self.assertFalse((root / "native-consumed.json").exists())

    def test_final_stdout_receipt_must_exist_once_and_match(self):
        receipt = {"schema": "game.host-native-candidate-import/v1", "source": {"commit": "a" * 40}}
        with tempfile.TemporaryDirectory() as folder:
            log = Path(folder) / "build.log"
            cases = ["no receipt\n", json.dumps(receipt) + "\n" + json.dumps(receipt) + "\n",
                     json.dumps({**receipt, "source": {"commit": "b" * 40}}) + "\n"]
            for text in cases:
                with self.subTest(text=text):
                    log.write_text(text)
                    with self.assertRaises(RuntimeError):
                        adapter.log_prefix_with_receipt(log, receipt)

    def test_final_stdout_evidence_binds_the_complete_observed_prefix(self):
        receipt = {"schema": "game.host-native-candidate-import/v1", "release_accepted": False}
        with tempfile.TemporaryDirectory() as folder:
            log = Path(folder) / "build.log"
            data = ("earlier real output\n" + json.dumps(receipt) + "\nResolving dependencies...\n").encode()
            log.write_bytes(data)
            evidence = adapter.log_prefix_with_receipt(log, receipt)
            self.assertEqual(evidence["bytes"], len(data))
            self.assertEqual(evidence["sha256"], hashlib.sha256(data).hexdigest())

    def test_resume_rejects_other_phase_or_nonce(self):
        with tempfile.TemporaryDirectory() as folder:
            control = Path(folder)
            phase = control / "native-consumed.json"
            phase.write_text("{}\n")
            expected = adapter.sha(phase)
            for nonce, value in [("other", expected), ("expected", "0" * 64)]:
                (control / "resume.json").write_text(json.dumps(
                    {"resume": True, "nonce": nonce, "phase_sha256": value}))
                with self.assertRaises(RuntimeError):
                    adapter.wait_for_resume(control, phase, expected, "expected", 1)

    def test_resume_rejects_a_changed_phase_file(self):
        with tempfile.TemporaryDirectory() as folder:
            control = Path(folder)
            phase = control / "native-consumed.json"
            phase.write_text("{}\n")
            expected = adapter.sha(phase)
            (control / "resume.json").write_text(json.dumps(
                {"resume": True, "nonce": "expected", "phase_sha256": expected}))
            phase.write_text('{"changed":true}\n')
            with self.assertRaises(RuntimeError):
                adapter.wait_for_resume(control, phase, expected, "expected", 1)

    def test_resume_accepts_only_the_exact_explicit_acknowledgment(self):
        with tempfile.TemporaryDirectory() as folder:
            control = Path(folder)
            phase = control / "native-consumed.json"
            phase.write_text("{}\n")
            expected = adapter.sha(phase)
            acknowledgment = {"resume": True, "nonce": "expected", "phase_sha256": expected}
            (control / "resume.json").write_text(json.dumps(acknowledgment))
            self.assertEqual(adapter.wait_for_resume(control, phase, expected, "expected", 1), acknowledgment)


    def handoff_fixture(self, root):
        host, candidate = root / "host", root / "candidate"
        assets = host / "android/app/src/main/assets"
        assets.mkdir(parents=True)
        (host / "build-proof").mkdir()
        (host / "config").mkdir()
        (host / "config/godot-source.json").write_text("{}")
        candidate.mkdir()
        (candidate / "candidate.json").write_text("{}")
        (candidate / "lumo3d.pck").write_bytes(b"original exact fixture pack")
        os.link(candidate / "lumo3d.pck", assets / "lumo_game.pck")
        descriptors = {}
        for key, name, content in [("source_sidecar", "lumo_game_source.json", "{}"),
                                    ("source_manifest", "source-files.json", "[]")]:
            file = candidate / name
            file.write_text(content)
            descriptors[key] = {"path": name, "bytes": file.stat().st_size, "sha256": adapter.sha(file)}
        (assets / "lumo_game_source.json").write_text("{}")
        receipt = {"native_candidate_sha256": adapter.sha(candidate / "candidate.json"), **descriptors}
        receipt_path = host / "build-proof/NATIVE-CANDIDATE-IMPORT.json"
        receipt_path.write_text(json.dumps(receipt))
        log = root / "build.log"
        log.write_bytes(b"unchanged original log prefix\n")
        pack = candidate / "lumo3d.pck"
        phase = {
            "receipt": receipt, "receipt_sha256": adapter.sha(receipt_path),
            "pck_hardlink": {"device": pack.stat().st_dev, "inode": pack.stat().st_ino,
                             "bytes": pack.stat().st_size, "sha256": adapter.sha(pack)},
            "build_log_prefix": {"path": str(log), "bytes": log.stat().st_size, "sha256": adapter.sha(log)},
            "generated_notices": {"status": "verified"},
        }
        return {"host": str(host), "candidate": str(candidate)}, phase

    def test_resumed_byte_recheck_needs_no_deleted_native_checkout_and_allows_log_append(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            config, phase = self.handoff_fixture(root)
            with (root / "build.log").open("ab") as stream:
                stream.write(b"new phase and preflight output\n")
            with mock.patch.object(adapter, "validate_generated_notices", return_value={"status": "verified"}) as check:
                adapter.verify_resumed_bytes(config, phase)
                check.assert_called_once()

    def test_resumed_byte_recheck_rejects_every_changed_original_input(self):
        targets = ["candidate/lumo3d.pck", "candidate/candidate.json",
                   "candidate/lumo_game_source.json", "candidate/source-files.json",
                   "host/android/app/src/main/assets/lumo_game_source.json",
                   "host/build-proof/NATIVE-CANDIDATE-IMPORT.json", "build.log"]
        for relative in targets:
            with self.subTest(path=relative), tempfile.TemporaryDirectory() as folder:
                root = Path(folder)
                config, phase = self.handoff_fixture(root)
                file = root / relative
                data = bytearray(file.read_bytes())
                data[0] ^= 1
                file.write_bytes(data)
                with mock.patch.object(adapter, "validate_generated_notices", return_value={"status": "verified"}):
                    with self.assertRaises(RuntimeError):
                        adapter.verify_resumed_bytes(config, phase)

    def test_resumed_byte_recheck_rejects_changed_original_notice_validation(self):
        with tempfile.TemporaryDirectory() as folder:
            config, phase = self.handoff_fixture(Path(folder))
            with mock.patch.object(adapter, "validate_generated_notices", return_value={"status": "changed"}):
                with self.assertRaises(RuntimeError):
                    adapter.verify_resumed_bytes(config, phase)

if __name__ == "__main__":
    unittest.main()

