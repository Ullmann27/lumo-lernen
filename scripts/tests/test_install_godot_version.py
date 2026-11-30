"""An existing host engine must satisfy the reviewed Godot release pin."""
from __future__ import annotations

import os
from pathlib import Path
import subprocess
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / "install_godot_for_build.sh"


class InstallGodotVersionTests(unittest.TestCase):
    def run_existing_engine(self, version: str, status: int = 0):
        with tempfile.TemporaryDirectory(prefix="lumo-godot-pin-") as directory:
            root = Path(directory)
            engine = root / "godot"
            engine.write_text(
                "#!/bin/sh\n"
                + "printf '%s\\n' '" + version + "'\n"
                + f"exit {status}\n",
                encoding="utf-8",
            )
            engine.chmod(0o755)
            download = root / "curl"
            download.write_text(
                "#!/bin/sh\nprintf '%s\\n' 'UNEXPECTED_DOWNLOAD' >&2\nexit 99\n",
                encoding="utf-8",
            )
            download.chmod(0o755)
            environment = os.environ.copy()
            environment["PATH"] = f"{root}:/usr/bin:/bin"
            return subprocess.run(
                ["bash", str(SCRIPT)],
                env=environment,
                capture_output=True,
                text=True,
                timeout=10,
                check=False,
            )

    def test_correct_version_text_does_not_authorize_different_binary(self):
        result = self.run_existing_engine("4.6.3.stable.official.7d41c59c4")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("binary SHA-256", result.stderr)
        self.assertNotIn("UNEXPECTED_DOWNLOAD", result.stderr)

    def test_stable_build_without_official_revision_is_rejected(self):
        result = self.run_existing_engine("4.6.3.stable")
        self.assertNotEqual(result.returncode, 0)

    def test_other_stable_build_revision_is_rejected(self):
        result = self.run_existing_engine("4.6.3.stable.official.000000000")
        self.assertNotEqual(result.returncode, 0)

    def test_newer_host_engine_cannot_silently_replace_the_pin(self):
        result = self.run_existing_engine("4.7.2.stable.official.ed1daf0bf")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Expected Godot 4.6.3-stable", result.stderr)
        self.assertNotIn("UNEXPECTED_DOWNLOAD", result.stderr)

    def test_older_host_engine_is_rejected(self):
        result = self.run_existing_engine("4.5.2.stable.official")
        self.assertNotEqual(result.returncode, 0)

    def test_similar_patch_number_is_not_the_exact_pin(self):
        result = self.run_existing_engine("4.6.30.stable.official")
        self.assertNotEqual(result.returncode, 0)

    def test_release_candidate_is_not_the_stable_release(self):
        result = self.run_existing_engine("4.6.3.rc1.official")
        self.assertNotEqual(result.returncode, 0)

    def test_failed_version_command_is_not_accepted(self):
        result = self.run_existing_engine("4.6.3.stable.official", status=7)
        self.assertEqual(result.returncode, 7)


if __name__ == "__main__":
    unittest.main()
