"""Exercise the shared shell builder's candidate handoff with command stubs.

These tests verify argument boundaries and existing ABI/signature-gate selection.
They do not build or execute an APK; the importer has separate real boundary tests.
"""
from pathlib import Path
import subprocess

from scripts.tests.test_local_arm64_build import LocalBuildFixture, ROOT


class NativeCandidateBuildHandoffTests(LocalBuildFixture):
    def check_handoff(self, local_arm64):
        native = self.work / "exact native checkout"
        proof = self.work / "unchanged native candidate"
        arguments = ["--repo", str(native), "--native-candidate", str(proof)]
        result = subprocess.run(
            ["bash", str(ROOT / "scripts/build_unified_apk.sh"), *arguments],
            cwd=self.work, env={**self.env, "LUMO_LOCAL_ARM64": local_arm64},
            capture_output=True, text=True, timeout=30,
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        exports = [entry for entry in self.commands("python3")
                   if entry["args"][:1] == ["scripts/export_embedded_game.py"]]
        self.assertEqual(len(exports), 1)
        self.assertEqual(exports[0]["args"], ["scripts/export_embedded_game.py", *arguments])
        self.assertEqual(self.commands("godot"), [])
        checks = [entry for entry in self.commands("python3")
                  if entry["args"][:1] == ["scripts/verify_unified_apk.py"]]
        self.assertEqual(len(checks), 1)
        if local_arm64 == "1":
            self.assertEqual(checks[0]["args"][-2:], ["--abi", "arm64-v8a"])
        else:
            self.assertNotIn("--abi", checks[0]["args"])

    def test_universal_builder_forwards_the_exact_native_candidate(self):
        self.check_handoff("0")

    def test_arm64_builder_forwards_the_same_candidate_to_the_same_verifier(self):
        self.check_handoff("1")
